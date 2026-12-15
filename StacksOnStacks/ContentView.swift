//
//  ContentView2.swift
//  StacksOnStacks
//
//  Created by Apoorv Mahajan on 12/11/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack{
            VStack (alignment: .leading, spacing:12)
            {
                Circle()
                    .frame(width: 15, alignment: .topTrailing)
                    .foregroundColor(.purple)
            }
            .padding()
            .frame(width: 400, alignment: .trailing)
//            .border(.black, width: 2)
            
            Spacer()
            
            VStack{
                HStack {
                    Circle()
                    Circle()
                    
                }
                Circle()
            }
            
            
            
            
            
            
            
            HStack{
                ZStack{
                    Circle()
                        .foregroundColor(.red)
                        .frame(width: 200)
                    Circle()
                        .foregroundColor(.green)
                        .frame(width:100)
                }
                ZStack{
                    Circle()
                        .foregroundColor(.yellow)
                        .frame(width: 200)
                    Circle()
                        .foregroundColor(.blue)
                        .frame(width: 100)
                }
                
            }
            .frame(width: 250)
            .padding()
            Spacer()
            
        }
    }
}

#Preview {
    ContentView()
}
