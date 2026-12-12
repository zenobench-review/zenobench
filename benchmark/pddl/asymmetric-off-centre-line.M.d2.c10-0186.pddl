(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 person11 person12 person13 person14 person15 person16 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 8)
         (= (citythreat city2) 2)
         (= (citythreat city3) 1)
         (= (citythreat city4) 8)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 121)
         (route city0 city1)
         (= (timeTerre city1 city0) 121)
         (route city1 city0)
         (= (timeTerre city5 city1) 211)
         (route city5 city1)
         (= (timeTerre city1 city5) 211)
         (route city1 city5)
         (= (timeTerre city1 city2) 126)
         (route city1 city2)
         (= (timeTerre city1 city3) 226)
         (route city1 city3)
         (= (timeTerre city1 city4) 220)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 218)
         (route city0 city2)
         (= (timeTerre city2 city0) 218)
         (route city2 city0)
         (= (timeTerre city5 city2) 279)
         (route city5 city2)
         (= (timeTerre city2 city5) 279)
         (route city2 city5)
         (= (timeTerre city2 city1) 126)
         (route city2 city1)
         (= (timeTerre city2 city3) 100)
         (route city2 city3)
         (= (timeTerre city2 city4) 346)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 311)
         (route city0 city3)
         (= (timeTerre city3 city0) 311)
         (route city3 city0)
         (= (timeTerre city5 city3) 356)
         (route city5 city3)
         (= (timeTerre city3 city5) 356)
         (route city3 city5)
         (= (timeTerre city3 city1) 226)
         (route city3 city1)
         (= (timeTerre city3 city2) 100)
         (route city3 city2)
         (= (timeTerre city3 city4) 446)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 182)
         (route city0 city4)
         (= (timeTerre city4 city0) 182)
         (route city4 city0)
         (= (timeTerre city5 city4) 251)
         (route city5 city4)
         (= (timeTerre city4 city5) 251)
         (route city4 city5)
         (= (timeTerre city4 city1) 220)
         (route city4 city1)
         (= (timeTerre city4 city2) 346)
         (route city4 city2)
         (= (timeTerre city4 city3) 446)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         (at person9 city0)
         (at person10 city0)
         (at person11 city0)
         (at person12 city0)
         (at person13 city0)
         (at person14 city0)
         (at person15 city0)
         (at person16 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at person5 city5)
         (at person6 city5)
         (at person7 city5)
         (at person8 city5)
         (at person9 city5)
         (at person10 city5)
         (at person11 city5)
         (at person12 city5)
         (at person13 city5)
         (at person14 city5)
         (at person15 city5)
         (at person16 city5)
         (at plane1 city5)
         (at plane2 city5)
         (at plane3 city5)
         (at plane4 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 121 218 311 182 
; Durations (C_G side) : 
; 211 279 356 251 
; Costs : 
; 8 2 1 8 
; Central flights : 
; 0 126 226 220 
; 126 0 100 346 
; 226 100 0 446 
; 220 346 446 0 